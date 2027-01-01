// Threads: each has a stack of its own, and one runs until it waits. So a lock is only a number, and
// who finds it taken leaves its stack until it is given back.
#include "native.h"
#include <errno.h>
#include <limits.h>
#include <pthread.h>
#include <stdlib.h>
#include <string.h>

// ---- waiting ----

// Who waits for something, beginning with who has waited longest; each of them is on the stack that
// waits. `Darwin/Threads.swift` has the same, and the same locks: Swift may wait for one that C has.
struct waiting {
    struct waiting *next;
    long stack;
    long told;
};

static void wait_begin(struct waiting *w, struct waiting **line) {
    w->next = 0;
    w->stack = __native_current(0);
    w->told = 0;
    while (*line) line = &(*line)->next;
    *line = w;
}
// Until somebody tells it, or until a time of `CLOCK_MONOTONIC` if that isn't 0: whether it was told
static int wait_end(struct waiting *w, struct waiting **line, unsigned long until) {
    if (until) __native_stack(NATIVE_WAKE_AT, w->stack, until);
    while (!w->told) {
        __native_stack(NATIVE_PARK, 0, 0);
        if (until && !w->told && __native_time() >= until) break;
    }
    if (until) __native_stack(NATIVE_WAKE_AT, w->stack, 0);
    if (w->told) return 1;
    while (*line != w) line = &(*line)->next;
    *line = w->next;
    return 0;
}
static void wait_in(struct waiting **line) {
    struct waiting w;
    wait_begin(&w, line);
    wait_end(&w, line, 0);
}
// Tells the first that waits, or all.
static void tell(struct waiting **line, int all) {
    do {
        struct waiting *w = *line;
        if (!w) return;
        *line = w->next;
        w->told = 1;
        __native_stack(NATIVE_WAKE, w->stack, 0);
    } while (all);
}

// ---- threads ----

#define NAME 64

struct thread {
    pthread_t serial;
    void *(*body)(void *);
    void *given, *result;
    size_t stack;
    int over, detached, no_cancel;
    // How much it matters to who uses the program, which has no effect here
    int qos, less;
    // One for each key, once it keeps something
    const void **values;
    struct waiting *line;
    struct thread *next;
    char name[NAME];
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

pthread_t pthread_self(void) { return (pthread_t)__native_current(1); }
int pthread_equal(pthread_t a, pthread_t b) { return a == b; }
int pthread_main_np(void) { return __native_current(1) == 1; }
int pthread_is_threaded_np(void) { return threads != 0; }
unsigned int pthread_mach_thread_np(pthread_t thread) { return (unsigned)(unsigned long)thread; }
int pthread_threadid_np(pthread_t thread, uint64_t *to) {
    *to = (uint64_t)(thread ? thread : pthread_self());
    return 0;
}
// Who waits for a time that is over goes on after all that are ready.
int sched_yield(void) {
#ifdef __IN_SWIFT
    long me = __native_current(0);
    __native_stack(NATIVE_WAKE_AT, me, 1);
    __native_stack(NATIVE_PARK, 0, 0);
    __native_stack(NATIVE_WAKE_AT, me, 0);
#endif
    return 0;
}
void pthread_yield_np(void) { sched_yield(); }

// How what a key keeps is ended; `used` is which keys there are, up to the last that there was.
static struct { void (*end)(void *); int used; } key_ends[PTHREAD_KEYS_MAX];
static unsigned keys;

static void forget(struct thread *t) {
    for (struct thread **p = &threads; *p; p = &(*p)->next)
        if (*p == t) {
            *p = t->next;
            break;
        }
    free(t->values);
    free(t);
}
static _Noreturn void end_thread(struct thread *t, void *result) {
    for (int turn = 0, some = 1; some && turn < PTHREAD_DESTRUCTOR_ITERATIONS; turn++) {
        some = 0;
        for (unsigned i = 0; t->values && i < keys; i++) {
            void *value = (void *)t->values[i];
            t->values[i] = 0;
            if (value && key_ends[i].end) {
                some = 1;
                key_ends[i].end(value);
            }
        }
    }
    t->result = result;
    t->over = 1;
    if (t->detached) forget(t);
    else tell(&t->line, 1);
    for (;;) __native_stack(NATIVE_END, 0, 0);
}
static void begin_thread(struct thread *t) {
    t->serial = pthread_self();
    end_thread(t, t->body(t->given));
}

// What a `pthread_attr_t` holds
struct attributes {
    long sig;
    size_t stack, guard;
    int detached, inherit, policy, priority;
    int qos, less;
};
_Static_assert(sizeof(struct attributes) <= sizeof(pthread_attr_t), "attributes");
#define ATTR_SIG 0x54484441
#define ATTRIBUTES(how) \
    struct attributes *a = (struct attributes *)(how); \
    if (a->sig != ATTR_SIG) return EINVAL
#define OTHERS_STACK (512 << 10)

int pthread_create(pthread_t *to, const pthread_attr_t *how, void *(*body)(void *), void *given) {
    const struct attributes *a = (const struct attributes *)how;
    if (a && a->sig != ATTR_SIG) return EINVAL;
    struct thread *t = calloc(1, sizeof *t);
    if (!t) return EAGAIN;
    t->body = body;
    t->given = given;
    t->stack = a ? a->stack : OTHERS_STACK;
    t->detached = a && a->detached == PTHREAD_CREATE_DETACHED;
    t->qos = a ? a->qos : 0;
    t->less = a ? a->less : 0;
    t->next = threads;
    threads = t;
    *to = t->serial = (pthread_t)__native_stack(NATIVE_NEW, (long)begin_thread, (long)t);
    return 0;
}
int pthread_join(pthread_t thread, void **result) {
    if (thread == pthread_self()) return EDEADLK;
    struct thread *t = thread_of(thread);
    if (!t) return ESRCH;
    if (t->detached) return EINVAL;
    while (!t->over) wait_in(&t->line);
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

int pthread_setname_np(const char *name) {
    if (strlen(name) >= NAME) {
        errno = ENAMETOOLONG;
        return -1;
    }
    strcpy(this_thread()->name, name);
    return 0;
}
int pthread_getname_np(pthread_t thread, char *to, size_t n) {
    struct thread *t = thread_of(thread);
    if (!t && thread != pthread_self()) return ESRCH;
    strlcpy(to, (t ? t : &others)->name, n);
    return 0;
}
size_t pthread_get_stacksize_np(pthread_t thread) {
    struct thread *t = thread_of(thread);
    return t ? t->stack : (long)thread == 1 ? 1 << 20 : OTHERS_STACK;
}

// Nobody is told to end, as there is no `pthread_cancel`: this only keeps what it was told.
int pthread_setcancelstate(int state, int *old) {
    if (state != PTHREAD_CANCEL_ENABLE && state != PTHREAD_CANCEL_DISABLE) return EINVAL;
    struct thread *t = this_thread();
    if (old) *old = !t->no_cancel;
    t->no_cancel = state == PTHREAD_CANCEL_DISABLE;
    return 0;
}
void pthread_testcancel(void) {}

// How many should run at once is a wish that has no effect on Apple's either.
static int concurrency;
int pthread_getconcurrency(void) { return concurrency; }
int pthread_setconcurrency(int n) {
    if (n < 0) return EINVAL;
    concurrency = n;
    return 0;
}
#define PRIORITY 31
int sched_get_priority_min(int policy) { return 15; }
int sched_get_priority_max(int policy) { return 47; }
int pthread_getschedparam(pthread_t thread, int *policy, struct sched_param *to) {
    *policy = SCHED_OTHER;
    to->sched_priority = PRIORITY;
    return 0;
}

static int is_qos(qos_class_t x, int less) {
    switch (x) {
    case QOS_CLASS_USER_INTERACTIVE: case QOS_CLASS_USER_INITIATED: case QOS_CLASS_DEFAULT:
    case QOS_CLASS_UTILITY: case QOS_CLASS_BACKGROUND: case QOS_CLASS_UNSPECIFIED:
        return less <= 0 && less >= QOS_MIN_RELATIVE_PRIORITY;
    }
    return 0;
}
static int qos_of(pthread_t thread, int *less) {
    int is_main = (long)thread == 1;
    struct thread *t = is_main ? &others : thread_of(thread);
    *less = t ? t->less : 0;
    return t && t->qos ? t->qos : is_main ? QOS_CLASS_USER_INTERACTIVE : QOS_CLASS_DEFAULT;
}
// What isn't one counts as if nothing had been said.
int pthread_attr_set_qos_class_np(pthread_attr_t *how, qos_class_t x, int less) {
    ATTRIBUTES(how);
    int good = is_qos(x, less);
    a->qos = good ? x : 0;
    a->less = good ? less : 0;
    return 0;
}
int pthread_attr_get_qos_class_np(pthread_attr_t *how, qos_class_t *to, int *less) {
    ATTRIBUTES(how);
    if (to) *to = a->qos;
    if (less) *less = a->less;
    return 0;
}
int pthread_set_qos_class_self_np(qos_class_t x, int less) {
    if (!is_qos(x, less)) return EINVAL;
    struct thread *t = this_thread();
    if (t != &others || pthread_main_np()) {
        t->qos = x;
        t->less = less;
    }
    return 0;
}
int pthread_get_qos_class_np(pthread_t thread, qos_class_t *to, int *less) {
    int l, x = qos_of(thread, &l);
    if (to) *to = x;
    if (less) *less = l;
    return 0;
}
qos_class_t qos_class_self(void) {
    int less;
    return qos_of(pthread_self(), &less);
}
qos_class_t qos_class_main(void) { return QOS_CLASS_USER_INTERACTIVE; }

// ---- locks ----

struct mutex {
    long sig;
    int held, kind;
    long owner;
    struct waiting *line;
};
_Static_assert(sizeof(struct mutex) <= sizeof(pthread_mutex_t), "mutex");

// Those of another kind begin with a word of their own until they are used. 0: nobody has made it.
static struct mutex *mutex_of(pthread_mutex_t *at) {
    struct mutex *m = (struct mutex *)at;
    if (m->sig == _PTHREAD_MUTEX_SIG_init) return m;
    if (m->sig == _PTHREAD_RECURSIVE_MUTEX_SIG_init) m->kind = PTHREAD_MUTEX_RECURSIVE;
    else if (m->sig == _PTHREAD_ERRORCHECK_MUTEX_SIG_init) m->kind = PTHREAD_MUTEX_ERRORCHECK;
    else return 0;
    m->sig = _PTHREAD_MUTEX_SIG_init;
    return m;
}

// What the attributes of all locks hold
struct lock_attributes {
    long sig;
    int kind;
};
#define LOCK_ATTR_SIG 0x4D545841
#define LOCK_ATTRIBUTES(how) \
    struct lock_attributes *a = (struct lock_attributes *)(how); \
    if (a->sig != LOCK_ATTR_SIG) return EINVAL

int pthread_mutex_init(pthread_mutex_t *at, const pthread_mutexattr_t *how) {
    if (how && how->__sig != LOCK_ATTR_SIG) return EINVAL;
    memset(at, 0, sizeof *at);
    at->__sig = _PTHREAD_MUTEX_SIG_init;
    if (how) ((struct mutex *)at)->kind = ((const struct lock_attributes *)how)->kind;
    return 0;
}
int pthread_mutex_destroy(pthread_mutex_t *at) {
    struct mutex *m = mutex_of(at);
    if (!m) return EINVAL;
    if (m->held) return EBUSY;
    m->sig = 0;
    return 0;
}

static int take(struct mutex *m, int wait) {
    long me = __native_current(1);
    if (m->held) {
        if (m->owner == me && m->kind == PTHREAD_MUTEX_RECURSIVE) {
            m->held++;
            return 0;
        }
        if (!wait) return EBUSY;
        if (m->owner == me && m->kind == PTHREAD_MUTEX_ERRORCHECK) return EDEADLK;
        while (m->held) wait_in(&m->line);
    }
    m->held = 1;
    m->owner = me;
    return 0;
}
int pthread_mutex_lock(pthread_mutex_t *at) {
    struct mutex *m = mutex_of(at);
    return m ? take(m, 1) : EINVAL;
}
int pthread_mutex_trylock(pthread_mutex_t *at) {
    struct mutex *m = mutex_of(at);
    return m ? take(m, 0) : EINVAL;
}
int pthread_mutex_unlock(pthread_mutex_t *at) {
    struct mutex *m = mutex_of(at);
    if (!m) return EINVAL;
    // Anybody may give back one of the first kind.
    if (m->kind && (!m->held || m->owner != __native_current(1))) return EPERM;
    if (m->held && --m->held == 0) tell(&m->line, 0);
    return 0;
}

static int begin_attributes(void *how) {
    *(struct lock_attributes *)how = (struct lock_attributes){LOCK_ATTR_SIG, PTHREAD_MUTEX_DEFAULT};
    return 0;
}
static int end_attributes(void *how) {
    LOCK_ATTRIBUTES(how);
    a->sig = 0;
    return 0;
}
static int get_shared(const void *how, int *to) {
    LOCK_ATTRIBUTES(how);
    *to = PTHREAD_PROCESS_PRIVATE;
    return 0;
}
static int set_shared(void *how, int x) {
    LOCK_ATTRIBUTES(how);
    if (x == PTHREAD_PROCESS_SHARED) __native_fail("not ready: a lock that processes share", 86);
    return x == PTHREAD_PROCESS_PRIVATE ? 0 : EINVAL;
}
int pthread_mutexattr_init(pthread_mutexattr_t *how) { return begin_attributes(how); }
int pthread_mutexattr_destroy(pthread_mutexattr_t *how) { return end_attributes(how); }
int pthread_mutexattr_getpshared(const pthread_mutexattr_t *how, int *to) { return get_shared(how, to); }
int pthread_mutexattr_setpshared(pthread_mutexattr_t *how, int x) { return set_shared(how, x); }
int pthread_condattr_init(pthread_condattr_t *how) { return begin_attributes(how); }
int pthread_condattr_destroy(pthread_condattr_t *how) { return end_attributes(how); }
int pthread_condattr_getpshared(const pthread_condattr_t *how, int *to) { return get_shared(how, to); }
int pthread_condattr_setpshared(pthread_condattr_t *how, int x) { return set_shared(how, x); }
int pthread_rwlockattr_init(pthread_rwlockattr_t *how) { return begin_attributes(how); }
int pthread_rwlockattr_destroy(pthread_rwlockattr_t *how) { return end_attributes(how); }
int pthread_rwlockattr_getpshared(const pthread_rwlockattr_t *how, int *to) { return get_shared(how, to); }
int pthread_rwlockattr_setpshared(pthread_rwlockattr_t *how, int x) { return set_shared(how, x); }
int pthread_mutexattr_settype(pthread_mutexattr_t *how, int kind) {
    LOCK_ATTRIBUTES(how);
    if (kind < 0 || kind > PTHREAD_MUTEX_RECURSIVE) return EINVAL;
    a->kind = kind;
    return 0;
}
int pthread_mutexattr_gettype(const pthread_mutexattr_t *how, int *to) {
    LOCK_ATTRIBUTES(how);
    *to = a->kind;
    return 0;
}
int pthread_mutexattr_getprotocol(const pthread_mutexattr_t *how, int *to) {
    LOCK_ATTRIBUTES(how);
    *to = PTHREAD_PRIO_NONE;
    return 0;
}

struct condition {
    long sig;
    struct waiting *line;
};
#define CONDITION(at) \
    struct condition *c = (struct condition *)(at); \
    if (c->sig != _PTHREAD_COND_SIG_init) return EINVAL

int pthread_cond_init(pthread_cond_t *at, const pthread_condattr_t *how) {
    memset(at, 0, sizeof *at);
    at->__sig = _PTHREAD_COND_SIG_init;
    return 0;
}
int pthread_cond_destroy(pthread_cond_t *at) {
    CONDITION(at);
    if (c->line) return EBUSY;
    c->sig = 0;
    return 0;
}
int pthread_cond_signal(pthread_cond_t *at) {
    CONDITION(at);
    tell(&c->line, 0);
    return 0;
}
int pthread_cond_broadcast(pthread_cond_t *at) {
    CONDITION(at);
    tell(&c->line, 1);
    return 0;
}
static int wait_on(pthread_cond_t *at, pthread_mutex_t *lock, unsigned long until) {
    CONDITION(at);
    struct mutex *m = mutex_of(lock);
    if (!m) return EINVAL;
    struct waiting w;
    wait_begin(&w, &c->line);
    int held = m->held;
    m->held = 0;
    tell(&m->line, 0);
    int told = wait_end(&w, &c->line, until);
    take(m, 1);
    m->held = held;
    return told ? 0 : ETIMEDOUT;
}
int pthread_cond_wait(pthread_cond_t *c, pthread_mutex_t *m) { return wait_on(c, m, 0); }
static long nanoseconds(const struct timespec *t) { return t->tv_sec * 1000000000L + t->tv_nsec; }
int pthread_cond_timedwait_relative_np(
    pthread_cond_t *c, pthread_mutex_t *m, const struct timespec *time) {
    long left = nanoseconds(time);
    return wait_on(c, m, __native_time() + (left > 0 ? left : 1));
}
int pthread_cond_timedwait(pthread_cond_t *c, pthread_mutex_t *m, const struct timespec *until) {
    if (until->tv_nsec < 0 || until->tv_nsec >= 1000000000) return EINVAL;
    struct timespec now;
    clock_gettime(CLOCK_REALTIME, &now);
    long left = nanoseconds(until) - nanoseconds(&now);
    return wait_on(c, m, __native_time() + (left > 0 ? left : 1));
}

// Many who read, or one who writes
struct both {
    long sig;
    int readers, writes;
    long writer;
    struct waiting *line;
};
#define BOTH(at) \
    struct both *l = (struct both *)(at); \
    if (l->sig != _PTHREAD_RWLOCK_SIG_init) return EINVAL

int pthread_rwlock_init(pthread_rwlock_t *at, const pthread_rwlockattr_t *how) {
    memset(at, 0, sizeof *at);
    at->__sig = _PTHREAD_RWLOCK_SIG_init;
    return 0;
}
int pthread_rwlock_destroy(pthread_rwlock_t *at) {
    BOTH(at);
    if (l->readers || l->writes) return EBUSY;
    l->sig = 0;
    return 0;
}
int pthread_rwlock_tryrdlock(pthread_rwlock_t *at) {
    BOTH(at);
    if (l->writes) return l->writer == __native_current(1) ? EDEADLK : EBUSY;
    l->readers++;
    return 0;
}
int pthread_rwlock_rdlock(pthread_rwlock_t *at) {
    BOTH(at);
    for (;;) {
        int why = pthread_rwlock_tryrdlock(at);
        if (why != EBUSY) return why;
        wait_in(&l->line);
    }
}
int pthread_rwlock_trywrlock(pthread_rwlock_t *at) {
    BOTH(at);
    if (l->writes) return l->writer == __native_current(1) ? EDEADLK : EBUSY;
    if (l->readers) return EBUSY;
    l->writes = 1;
    l->writer = __native_current(1);
    return 0;
}
int pthread_rwlock_wrlock(pthread_rwlock_t *at) {
    BOTH(at);
    for (;;) {
        int why = pthread_rwlock_trywrlock(at);
        if (why != EBUSY) return why;
        wait_in(&l->line);
    }
}
int pthread_rwlock_unlock(pthread_rwlock_t *at) {
    BOTH(at);
    if (l->writes) l->writes = 0;
    else if (l->readers) l->readers--;
    if (!l->readers) tell(&l->line, 1);
    return 0;
}

// Its first word says whether it has begun and whether it is over.
struct once {
    long sig;
    struct waiting *line;
};
enum { BEGUN = 1, DONE };
int pthread_once(pthread_once_t *at, void (*call)(void)) {
    struct once *o = (struct once *)at;
    if (o->sig == DONE) return 0;
    if (o->sig == BEGUN) {
        while (o->sig != DONE) wait_in(&o->line);
        return 0;
    }
    o->sig = BEGUN;
    call();
    o->sig = DONE;
    tell(&o->line, 1);
    return 0;
}

// ---- what each thread keeps ----

// They are counted from 1 on.
static int is_key(pthread_key_t key) { return key && key <= keys && key_ends[key - 1].used; }

int pthread_key_create(pthread_key_t *to, void (*end)(void *)) {
    unsigned i = 0;
    while (i < keys && key_ends[i].used) i++;
    if (i == PTHREAD_KEYS_MAX) return EAGAIN;
    if (i == keys) keys++;
    key_ends[i].end = end;
    key_ends[i].used = 1;
    *to = i + 1;
    return 0;
}
int pthread_key_delete(pthread_key_t key) {
    if (!is_key(key)) return EINVAL;
    key_ends[key - 1].end = 0;
    key_ends[key - 1].used = 0;
    if (others.values) others.values[key - 1] = 0;
    for (struct thread *t = threads; t; t = t->next)
        if (t->values) t->values[key - 1] = 0;
    return 0;
}
void *pthread_getspecific(pthread_key_t key) {
    const void **values = this_thread()->values;
    return is_key(key) && values ? (void *)values[key - 1] : 0;
}
int pthread_setspecific(pthread_key_t key, const void *x) {
    if (!is_key(key)) return EINVAL;
    struct thread *t = this_thread();
    if (!t->values) {
        if (!x) return 0;
        t->values = calloc(PTHREAD_KEYS_MAX, sizeof *t->values);
        if (!t->values) return ENOMEM;
    }
    t->values[key - 1] = x;
    return 0;
}

// ---- how a thread is to be ----

int pthread_attr_init(pthread_attr_t *how) {
    memset(how, 0, sizeof *how);
    *(struct attributes *)how = (struct attributes){
        ATTR_SIG, OTHERS_STACK, PTHREAD_STACK_MIN, PTHREAD_CREATE_JOINABLE, PTHREAD_INHERIT_SCHED,
        SCHED_OTHER, PRIORITY};
    return 0;
}
int pthread_attr_destroy(pthread_attr_t *how) {
    ATTRIBUTES(how);
    a->sig = 0;
    return 0;
}
int pthread_attr_setdetachstate(pthread_attr_t *how, int state) {
    ATTRIBUTES(how);
    if (state != PTHREAD_CREATE_JOINABLE && state != PTHREAD_CREATE_DETACHED) return EINVAL;
    a->detached = state;
    return 0;
}
int pthread_attr_getdetachstate(const pthread_attr_t *how, int *to) {
    ATTRIBUTES(how);
    *to = a->detached;
    return 0;
}
int pthread_attr_setstacksize(pthread_attr_t *how, size_t n) {
    ATTRIBUTES(how);
    if (n < PTHREAD_STACK_MIN || n % PTHREAD_STACK_MIN) return EINVAL;
    a->stack = n;
    return 0;
}
int pthread_attr_getstacksize(const pthread_attr_t *how, size_t *to) {
    ATTRIBUTES(how);
    *to = a->stack;
    return 0;
}
int pthread_attr_setguardsize(pthread_attr_t *how, size_t n) {
    ATTRIBUTES(how);
    if (n % PTHREAD_STACK_MIN) return EINVAL;
    a->guard = n;
    return 0;
}
int pthread_attr_getguardsize(const pthread_attr_t *how, size_t *to) {
    ATTRIBUTES(how);
    *to = a->guard;
    return 0;
}
int pthread_attr_setinheritsched(pthread_attr_t *how, int x) {
    ATTRIBUTES(how);
    if (x != PTHREAD_INHERIT_SCHED && x != PTHREAD_EXPLICIT_SCHED) return EINVAL;
    a->inherit = x;
    return 0;
}
int pthread_attr_getinheritsched(const pthread_attr_t *how, int *to) {
    ATTRIBUTES(how);
    *to = a->inherit;
    return 0;
}
int pthread_attr_setschedpolicy(pthread_attr_t *how, int x) {
    ATTRIBUTES(how);
    if (x != SCHED_OTHER && x != SCHED_RR && x != SCHED_FIFO) return EINVAL;
    a->policy = x;
    return 0;
}
int pthread_attr_getschedpolicy(const pthread_attr_t *how, int *to) {
    ATTRIBUTES(how);
    *to = a->policy;
    return 0;
}
int pthread_attr_setschedparam(pthread_attr_t *how, const struct sched_param *x) {
    ATTRIBUTES(how);
    a->priority = x->sched_priority;
    return 0;
}
int pthread_attr_getschedparam(const pthread_attr_t *how, struct sched_param *to) {
    ATTRIBUTES(how);
    to->sched_priority = a->priority;
    return 0;
}
int pthread_attr_setscope(pthread_attr_t *how, int x) {
    ATTRIBUTES(how);
    return x == PTHREAD_SCOPE_SYSTEM ? 0 : x == PTHREAD_SCOPE_PROCESS ? ENOTSUP : EINVAL;
}
int pthread_attr_getscope(const pthread_attr_t *how, int *to) {
    ATTRIBUTES(how);
    *to = PTHREAD_SCOPE_SYSTEM;
    return 0;
}
