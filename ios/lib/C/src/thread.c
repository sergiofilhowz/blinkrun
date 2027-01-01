// Threads: each has a stack of its own, and one runs until it waits. So a lock is only a number, and
// who finds it taken leaves its stack until it is given back.
#include "native.h"
#include <errno.h>
#include <limits.h>
#include <pthread.h>
#include <stdlib.h>
#include <string.h>
#include <sys/prctl.h>

struct thread {
    pthread_t serial;
    void *(*body)(void *);
    void *given, *result;
    int over, detached;
    const void *values[PTHREAD_KEYS_MAX];
    struct thread *next;
};
// All that C hasn't made itself
static struct thread others;
static struct thread *threads;

static struct thread *thread_of(pthread_t serial) {
    for (struct thread *t = threads; t; t = t->next)
        if (t->serial == serial) return t;
    return 0;
}
static struct thread *this_thread(void) {
    struct thread *t = threads ? thread_of(pthread_self()) : 0;
    return t ? t : &others;
}

// ---- waiting ----

// Who waits for what; each of them is on the stack that waits.
struct waiting {
    const void *on;
    long stack;
    int told;
    struct waiting *next;
};
static struct waiting *waiting;

static void wait_begin(struct waiting *w, const void *on) {
    w->on = on;
    w->stack = __native_current(0);
    w->told = 0;
    w->next = 0;
    struct waiting **p = &waiting;
    while (*p) p = &(*p)->next;
    *p = w;
}
// Until somebody tells it, or until a time of `CLOCK_MONOTONIC` if that isn't 0: whether it was told
static int wait_end(struct waiting *w, unsigned long until) {
    if (until) __native_stack(NATIVE_WAKE_AT, w->stack, until);
    while (!w->told) {
        __native_stack(NATIVE_PARK, 0, 0);
        if (until && !w->told && __native_time() >= until) break;
    }
    if (until) __native_stack(NATIVE_WAKE_AT, w->stack, 0);
    if (w->told) return 1;
    for (struct waiting **p = &waiting; *p; p = &(*p)->next)
        if (*p == w) {
            *p = w->next;
            break;
        }
    return 0;
}
static void wait_for(const void *on) {
    struct waiting w;
    wait_begin(&w, on);
    wait_end(&w, 0);
}
// Tells the first that waits for this, or all.
static void tell(const void *on, int all) {
    struct waiting **p = &waiting;
    while (*p) {
        struct waiting *w = *p;
        if (w->on != on) {
            p = &w->next;
            continue;
        }
        *p = w->next;
        w->told = 1;
        __native_stack(NATIVE_WAKE, w->stack, 0);
        if (!all) return;
    }
}

// ---- threads ----

pthread_t pthread_self(void) { return __native_current(1); }
int pthread_equal(pthread_t a, pthread_t b) { return a == b; }

static void (*key_ends[PTHREAD_KEYS_MAX])(void *);
static unsigned keys;

static void forget(struct thread *t) {
    for (struct thread **p = &threads; *p; p = &(*p)->next)
        if (*p == t) {
            *p = t->next;
            break;
        }
    free(t);
}
static _Noreturn void end_thread(struct thread *t, void *result) {
    for (int turn = 0, some = 1; some && turn < 4; turn++) {
        some = 0;
        for (unsigned i = 0; i < keys; i++) {
            void *value = (void *)t->values[i];
            t->values[i] = 0;
            if (value && key_ends[i]) {
                some = 1;
                key_ends[i](value);
            }
        }
    }
    t->result = result;
    t->over = 1;
    if (t->detached) forget(t);
    else tell(t, 1);
    for (;;) __native_stack(NATIVE_END, 0, 0);
}
static void begin_thread(struct thread *t) {
    t->serial = pthread_self();
    end_thread(t, t->body(t->given));
}

struct attributes { size_t stack; int detached; };

int pthread_create(pthread_t *to, const pthread_attr_t *how, void *(*body)(void *), void *given) {
    struct thread *t = calloc(1, sizeof *t);
    if (!t) return EAGAIN;
    t->body = body;
    t->given = given;
    t->detached = how && ((const struct attributes *)how)->detached == PTHREAD_CREATE_DETACHED;
    t->next = threads;
    threads = t;
    *to = t->serial = __native_stack(NATIVE_NEW, (long)begin_thread, (long)t);
    return 0;
}
int pthread_join(pthread_t thread, void **result) {
    struct thread *t = thread_of(thread);
    if (!t) return ESRCH;
    if (t->detached) return EINVAL;
    if (thread == pthread_self()) return EDEADLK;
    while (!t->over) wait_for(t);
    if (result) *result = t->result;
    forget(t);
    return 0;
}
int pthread_detach(pthread_t thread) {
    struct thread *t = thread_of(thread);
    if (!t) return ESRCH;
    if (t->detached) return EINVAL;
    t->detached = 1;
    if (t->over) forget(t);
    return 0;
}
void pthread_exit(void *result) {
    struct thread *t = this_thread();
    if (t == &others) __native_fail("pthread_exit: not in a thread that C has made", 134);
    end_thread(t, result);
}

// No process is made out of another one here: what should run then never does.
int pthread_atfork(void (*before)(void), void (*in_parent)(void), void (*in_child)(void)) { return 0; }

// ---- locks ----

int pthread_mutex_init(pthread_mutex_t *m, const pthread_mutexattr_t *how) {
    memset(m, 0, sizeof *m);
    if (how) m->__data.__kind = how->__align;
    return 0;
}
int pthread_mutex_destroy(pthread_mutex_t *m) { return m->__data.__held ? EBUSY : 0; }

int pthread_mutex_lock(pthread_mutex_t *m) {
    pthread_t me = __native_current(1);
    if (m->__data.__held && m->__data.__owner == me) {
        if (m->__data.__kind == PTHREAD_MUTEX_ERRORCHECK) return EDEADLK;
        if (m->__data.__kind != PTHREAD_MUTEX_RECURSIVE)
            __native_fail("a lock is taken again by who has it", 134);
    } else {
        while (m->__data.__held) wait_for(m);
    }
    m->__data.__held++;
    m->__data.__owner = me;
    return 0;
}

int pthread_mutex_trylock(pthread_mutex_t *m) {
    pthread_t me = __native_current(1);
    int again = m->__data.__owner == me && m->__data.__kind == PTHREAD_MUTEX_RECURSIVE;
    if (m->__data.__held && !again) return EBUSY;
    m->__data.__held++;
    m->__data.__owner = me;
    return 0;
}

int pthread_mutex_unlock(pthread_mutex_t *m) {
    if (!m->__data.__held) return EPERM;
    if (--m->__data.__held == 0 && waiting) tell(m, 0);
    return 0;
}

int pthread_mutexattr_init(pthread_mutexattr_t *how) { return how->__align = 0; }
int pthread_mutexattr_destroy(pthread_mutexattr_t *how) { return 0; }
int pthread_mutexattr_settype(pthread_mutexattr_t *how, int kind) {
    how->__align = kind;
    return 0;
}
int pthread_mutexattr_gettype(const pthread_mutexattr_t *how, int *kind) {
    *kind = how->__align;
    return 0;
}

int pthread_cond_init(pthread_cond_t *c, const pthread_condattr_t *how) {
    memset(c, 0, sizeof *c);
    if (how) c->__data.__clock = how->__align;
    return 0;
}
int pthread_cond_destroy(pthread_cond_t *c) { return 0; }
int pthread_cond_signal(pthread_cond_t *c) {
    if (waiting) tell(c, 0);
    return 0;
}
int pthread_cond_broadcast(pthread_cond_t *c) {
    if (waiting) tell(c, 1);
    return 0;
}
static int wait_on(pthread_cond_t *c, pthread_mutex_t *m, unsigned long until) {
    struct waiting w;
    wait_begin(&w, c);
    int held = m->__data.__held;
    m->__data.__held = 1;
    pthread_mutex_unlock(m);
    int told = wait_end(&w, until);
    pthread_mutex_lock(m);
    m->__data.__held = held;
    return told ? 0 : ETIMEDOUT;
}
int pthread_cond_wait(pthread_cond_t *c, pthread_mutex_t *m) { return wait_on(c, m, 0); }
static long nanoseconds(const struct timespec *t) { return t->tv_sec * 1000000000L + t->tv_nsec; }
static int wait_so_long(pthread_cond_t *c, pthread_mutex_t *m, long left) {
    return wait_on(c, m, __native_time() + (left > 0 ? left : 1));
}
int pthread_cond_timedwait(pthread_cond_t *c, pthread_mutex_t *m, const struct timespec *until) {
    if (until->tv_nsec < 0 || until->tv_nsec >= 1000000000) return EINVAL;
    struct timespec now;
    clock_gettime(c->__data.__clock, &now);
    return wait_so_long(c, m, nanoseconds(until) - nanoseconds(&now));
}
#ifdef __APPLE__
int pthread_cond_timedwait_relative_np(
    pthread_cond_t *c, pthread_mutex_t *m, const struct timespec *left) {
    return wait_so_long(c, m, nanoseconds(left));
}
#endif
int pthread_condattr_init(pthread_condattr_t *how) { return how->__align = 0; }
int pthread_condattr_destroy(pthread_condattr_t *how) { return 0; }
int pthread_condattr_setclock(pthread_condattr_t *how, clockid_t clock) {
    how->__align = clock;
    return 0;
}

int pthread_rwlock_init(pthread_rwlock_t *l, const pthread_rwlockattr_t *how) {
    memset(l, 0, sizeof *l);
    return 0;
}
int pthread_rwlock_destroy(pthread_rwlock_t *l) { return 0; }
int pthread_rwlock_tryrdlock(pthread_rwlock_t *l) {
    if (l->__data.__writer) return EBUSY;
    l->__data.__readers++;
    return 0;
}
int pthread_rwlock_rdlock(pthread_rwlock_t *l) {
    while (pthread_rwlock_tryrdlock(l)) wait_for(l);
    return 0;
}
int pthread_rwlock_trywrlock(pthread_rwlock_t *l) {
    if (l->__data.__writer || l->__data.__readers) return EBUSY;
    l->__data.__writer = 1;
    return 0;
}
int pthread_rwlock_wrlock(pthread_rwlock_t *l) {
    while (pthread_rwlock_trywrlock(l)) wait_for(l);
    return 0;
}
int pthread_rwlock_unlock(pthread_rwlock_t *l) {
    if (l->__data.__writer) l->__data.__writer = 0;
    else if (l->__data.__readers) l->__data.__readers--;
    if (waiting && !l->__data.__readers) tell(l, 1);
    return 0;
}

int pthread_once(pthread_once_t *once, void (*call)(void)) {
    if (!*once) {
        *once = 1;
        call();
    }
    return 0;
}

int pthread_key_create(pthread_key_t *to, void (*end)(void *)) {
    if (keys == PTHREAD_KEYS_MAX) return EAGAIN;
    key_ends[keys] = end;
    *to = keys++;
    return 0;
}
int pthread_key_delete(pthread_key_t key) {
    key_ends[key] = 0;
    others.values[key] = 0;
    for (struct thread *t = threads; t; t = t->next) t->values[key] = 0;
    return 0;
}
void *pthread_getspecific(pthread_key_t key) { return (void *)this_thread()->values[key]; }
int pthread_setspecific(pthread_key_t key, const void *x) {
    this_thread()->values[key] = x;
    return 0;
}

int pthread_attr_init(pthread_attr_t *how) {
    memset(how, 0, sizeof *how);
    ((struct attributes *)how)->stack = 1 << 20;
    return 0;
}
int pthread_attr_destroy(pthread_attr_t *how) { return 0; }
int pthread_attr_setdetachstate(pthread_attr_t *how, int state) {
    ((struct attributes *)how)->detached = state;
    return 0;
}
int pthread_attr_setstacksize(pthread_attr_t *how, size_t n) {
    ((struct attributes *)how)->stack = n;
    return 0;
}
int pthread_attr_getstacksize(const pthread_attr_t *how, size_t *to) {
    *to = ((const struct attributes *)how)->stack;
    return 0;
}

#ifdef __APPLE__
int pthread_setname_np(const char *name) { return prctl(PR_SET_NAME, name) ? errno : 0; }
#else
int pthread_setname_np(pthread_t thread, const char *name) {
    if (strlen(name) > 15) return ERANGE;
    return prctl(PR_SET_NAME, name) ? errno : 0;
}
#endif
int pthread_getname_np(pthread_t thread, char *to, size_t n) {
    char name[16];
    if (prctl(PR_GET_NAME, name)) return errno;
    return strlcpy(to, name, n) < n ? 0 : ERANGE;
}
int pthread_setaffinity_np(pthread_t thread, size_t n, const cpu_set_t *set) {
    return sched_setaffinity(0, n, set) ? errno : 0;
}
int pthread_getaffinity_np(pthread_t thread, size_t n, cpu_set_t *set) {
    return sched_getaffinity(0, n, set) ? errno : 0;
}
