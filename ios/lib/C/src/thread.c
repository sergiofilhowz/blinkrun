// One thread runs all of a program, so that a lock is only a number. Who waits for another thread
// would wait forever, and is told so.
#include "native.h"
#include <errno.h>
#include <limits.h>
#include <pthread.h>
#include <stdlib.h>
#include <string.h>
#include <sys/prctl.h>

pthread_t pthread_self(void) { return 1; }
int pthread_equal(pthread_t a, pthread_t b) { return a == b; }

int pthread_mutex_init(pthread_mutex_t *m, const pthread_mutexattr_t *how) {
    memset(m, 0, sizeof *m);
    if (how) m->__data.__kind = how->__align;
    return 0;
}
int pthread_mutex_destroy(pthread_mutex_t *m) { return m->__data.__held ? EBUSY : 0; }

int pthread_mutex_lock(pthread_mutex_t *m) {
    if (m->__data.__held && m->__data.__kind != PTHREAD_MUTEX_RECURSIVE) {
        if (m->__data.__kind == PTHREAD_MUTEX_ERRORCHECK) return EDEADLK;
        __native_fail("a lock is taken again by who has it", 134);
    }
    m->__data.__held++;
    return 0;
}

int pthread_mutex_trylock(pthread_mutex_t *m) {
    if (m->__data.__held && m->__data.__kind != PTHREAD_MUTEX_RECURSIVE) return EBUSY;
    m->__data.__held++;
    return 0;
}

int pthread_mutex_unlock(pthread_mutex_t *m) {
    if (!m->__data.__held) return EPERM;
    m->__data.__held--;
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
    return 0;
}
int pthread_cond_destroy(pthread_cond_t *c) { return 0; }
int pthread_cond_signal(pthread_cond_t *c) { return 0; }
int pthread_cond_broadcast(pthread_cond_t *c) { return 0; }
int pthread_cond_wait(pthread_cond_t *c, pthread_mutex_t *m) {
    __native_fail("pthread_cond_wait: nobody else is there who could wake it", 134);
}
int pthread_cond_timedwait(pthread_cond_t *c, pthread_mutex_t *m, const struct timespec *until) {
    clock_nanosleep(CLOCK_REALTIME, TIMER_ABSTIME, until, 0);
    return ETIMEDOUT;
}
int pthread_condattr_init(pthread_condattr_t *how) { return how->__align = 0; }
int pthread_condattr_destroy(pthread_condattr_t *how) { return 0; }
int pthread_condattr_setclock(pthread_condattr_t *how, clockid_t clock) { return 0; }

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
    return pthread_rwlock_tryrdlock(l) ? EDEADLK : 0;
}
int pthread_rwlock_trywrlock(pthread_rwlock_t *l) {
    if (l->__data.__writer || l->__data.__readers) return EBUSY;
    l->__data.__writer = 1;
    return 0;
}
int pthread_rwlock_wrlock(pthread_rwlock_t *l) {
    return pthread_rwlock_trywrlock(l) ? EDEADLK : 0;
}
int pthread_rwlock_unlock(pthread_rwlock_t *l) {
    if (l->__data.__writer) l->__data.__writer = 0;
    else if (l->__data.__readers) l->__data.__readers--;
    return 0;
}

int pthread_once(pthread_once_t *once, void (*call)(void)) {
    if (!*once) {
        *once = 1;
        call();
    }
    return 0;
}

static const void *values[PTHREAD_KEYS_MAX];
static unsigned keys;

int pthread_key_create(pthread_key_t *to, void (*end)(void *)) {
    if (keys == PTHREAD_KEYS_MAX) return EAGAIN;
    *to = keys++;
    return 0;
}
int pthread_key_delete(pthread_key_t key) {
    values[key] = 0;
    return 0;
}
void *pthread_getspecific(pthread_key_t key) { return (void *)values[key]; }
int pthread_setspecific(pthread_key_t key, const void *x) {
    values[key] = x;
    return 0;
}

struct attributes { size_t stack; int detached; };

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
